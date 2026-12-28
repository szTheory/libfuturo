// SPDX-License-Identifier: Apache-2.0
// Assemble only the hosted NES fixture from a verified, pinned browser core.
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const [core, output] = process.argv.slice(2);
if (!core || !output) throw new Error("Usage: node scripts/build-hosted-nes.mjs CORE_DIR NEW_OUTPUT_DIR");
const digest = data => createHash("sha256").update(data).digest("hex");
const source = new URL("../examples/browser-player/", import.meta.url);
const manifest = JSON.parse(readFileSync(join(core, "manifest.json")));
const nes = manifest.cores.find(entry => entry.core === "nesturbator");
if (nes?.sourceRevision !== "19556cf174d65aee0793b61d188b3ae3e6a25ba3" || nes.behaviorRevision !== 26) {
  throw new Error("Expected Nesturbator 0.1.38");
}
const files = [];
mkdirSync(output);
function add(name, role, data) {
  writeFileSync(join(output, name), data, { flag: "wx" });
  files.push({ name, role, bytes: data.length, sha256: digest(data) });
}
add("index.html", "entry", Buffer.from(`<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>FuturoPlayer</title>
<link rel="stylesheet" href="hosted.css"><script type="module" src="hosted.mjs"></script>
</head><body><canvas tabindex="0" aria-label="Game screen" hidden></canvas></body></html>
`));
add("hosted.css", "css", Buffer.from("body { margin: 0; height: 100vh; background: black; overflow: hidden; }\n"));
for (const [name, role] of [
  ["hosted.mjs", "hosted"], ["libfuturo-player.mjs", "player"], ["saves.mjs", "saves"],
  ["core-protocol.mjs", "core-protocol"], ["pacing.mjs", "pacing"], ["core-worker.mjs", "worker"],
  ["worker-host.mjs", "worker-host"], ["in-process-host.mjs", "host"], ["audio-worklet.mjs", "audioWorklet"],
]) add(name, role, readFileSync(new URL(name, source)));
for (const role of ["nes-module", "nes-wasm", "license", "notice"]) {
  const entry = manifest.files.find(file => file.role === role);
  const data = readFileSync(join(core, entry.name));
  if (data.length !== entry.bytes || digest(data) !== entry.sha256) throw new Error("Changed " + role);
  add(role === "license" ? "LICENSE.txt" : entry.name, role, data);
}
const result = { format: "libfuturo-web-release-v1", moduleVersion: "0.7.4-hosted.2", entry: "index.html", files, cores: [nes] };
const bytes = Buffer.from(JSON.stringify(result, null, 2) + "\n");
writeFileSync(join(output, "manifest.json"), bytes, { flag: "wx" });
console.log(digest(bytes));
