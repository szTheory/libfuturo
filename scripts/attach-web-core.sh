#!/usr/bin/env bash
set -euo pipefail
# Attach the optional core to a local development payload only.
if [[ -n "${2:-}" ]]; then
  node --input-type=module - "$1" "$2" "$3" <<'NODE'
import { readFileSync, writeFileSync, renameSync } from "node:fs";
import { join } from "node:path";
import { createHash } from "node:crypto";
const [source, target, system] = process.argv.slice(2);
const path = join(target, "manifest.json");
const manifest = JSON.parse(readFileSync(path));
const plugins = {
  a78: {core: "muhtari", version: "0.18.2", sourceRevision: "9a16023de2c5445653d877c4af3ca4ed051c451b",
    apiRevision: 8, behaviorRevision: 9, profiles: ["muhtari-ntsc-v2", "muhtari-pal-v1"],
    configurations: ["muhtari-ntsc-play", "muhtari-pal-play", "muhtari-ntsc-play-savekey", "muhtari-pal-play-savekey"]},
  nes: {core: "nesturbator", version: "0.1.55", sourceRevision: "8e5eea24386821d6f9d64197fb11a2be4189f6ed",
    behaviorRevision: 31, profiles: ["nesturbator-ntsc-v1", "nesturbator-pal-v1"], configurations: ["nesturbator-default"]},
  md: {core: "genewhip", version: "0.9.1", sourceRevision: "079aabf344f2ee8124144ca47478fea3ab577e04", buildId: "web-genewhip-0.9.1-v1",
    behaviorRevision: 1, profiles: ["genewhip-ntsc-v1"], configurations: ["genewhip-va3-ntsc-u-linear", "genewhip-va3-ntsc-u-sram8k"]},
  gb: {core: "gabbaboy", version: "0.7.1", sourceRevision: "8125c53e39102f98e68c29974dbc8e8fb6bebae6", buildId: "web-gb-0.7.1-v1",
    behaviorRevision: 4, profiles: ["gb-dmg-v1", "gb-cgb-v1"], configurations: ["gb-dmg-default", "gb-cgb-default"]},
  sms: {core: "cogmaster", version: "0.44.1", sourceRevision: "ce0bbf73fff659c30f5f651fee43f42b46245302", buildId: "web-sms-0.44.1-v1",
    behaviorRevision: 1, profiles: ["sms-ntsc-v1", "gg-ntsc-v1"], configurations: ["sms2-export-ntsc-fm-off", "gg-export-ntsc-native-fm-off"]},
  pce: {core: "duospool", version: "v1.24-preview.2", sourceRevision: "19beeed9e7dda6fa48be9b0bbf682ccf59c95b4d",
    buildId: "duospool-libfuturo-v1.24-preview.2+19beeed9e7dd",
    behaviorRevision: 1, profiles: ["duospool-pce-hucard-2btn-v1"], configurations: ["duospool-hucard-default", "duospool-hucard-pc-engine"]},
  ws: {core: "awebird", version: "1.13.0", sourceRevision: "f21b44715eefa70d473332cb307a0a04d80ff63b",
    buildId: "web-awebird-f21b44715eef-v1",
    behaviorRevision: 1, profiles: ["ws-v1", "wsc-v1"], configurations: ["ws-default", "wsc-default"]},
  ngpc: {core: "geosatchel", version: "0.23.1", sourceRevision: "4af406df89ce94f452360de1f8052b84606d5432",
    behaviorRevision: 2, profiles: ["geosatchel-ngpc-diagnostic-v1"], configurations: ["ngpc-package-boot"]},
  neogeo: {core: "glueyneo", version: "0.7.0", sourceRevision: "dc81ada49db5f1b1c850e10953e0f543a6127408",
    behaviorRevision: 1, profiles: ["glueyneo-mvs-v1"], configurations: ["glueyneo-mvs-v1-rgb24"]},
};
const plugin = plugins[system];
if (!plugin) throw new Error("Unknown local core");
manifest.cores = manifest.cores.filter(entry => entry.core !== plugin.core);
manifest.cores.push({ apiRevision: 1, abiRevision: 1, buildId: "web-" + plugin.core + "-" + plugin.version + "-v1", ...plugin });
// The PC Engine provider's module also imports two files by name.
const stem = "libfuturo-" + (system === "a78" ? "a7800" : system);
const parts = [[stem + ".mjs", system + "-module"], [stem + ".wasm", system + "-wasm"],
  ...(system === "pce" ? [["candidate.mjs", "pce-candidate"], ["facade.mjs", "pce-facade"]] : [])];
const roles = parts.map(([, role]) => role);
manifest.files = manifest.files.filter(file => !roles.includes(file.role));
for (const [name, role] of parts) {
  const data = readFileSync(join(source, name));
  writeFileSync(join(target, name), data);
  manifest.files.push({ name, role, bytes: data.length, sha256: createHash("sha256").update(data).digest("hex") });
}
writeFileSync(path + ".tmp", JSON.stringify(manifest, null, 2) + "\n");
renameSync(path + ".tmp", path);
NODE
fi
