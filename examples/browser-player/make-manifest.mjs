// SPDX-License-Identifier: Apache-2.0
// Builds the browser player's release manifest and proves the folder has no
// hidden path coupling by copying it with every non-entry file renamed by its
// digest and a rewritten manifest.
import { createHash } from "node:crypto";
import {
  copyFileSync, existsSync, mkdirSync, readFileSync, renameSync, statSync, writeFileSync,
} from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export const FORMAT = "libfuturo-web-release-v1";
export const ROOT = fileURLToPath(new URL("../../", import.meta.url));

// Every shipped file and its role. boot.mjs and hosted.mjs read the manifest to
// learn each name, so a clean copy may rename everything except the files whose
// names an HTML page references directly: the two pages, their scripts and
// hosted.css, and the two ink-only logos. manifest.json itself is never listed.
const ASSETS = [
  ["index.html", "entry"],
  ["boot.mjs", "entry"],
  // Hosted mode: the page a host application drives, as hosted.html?hosted=1.
  ["hosted.html", "entry"],
  ["hosted.mjs", "hosted"],
  ["hosted.css", "entry"],
  ["futuroplayer-logo-one-color-white.svg", "entry"],
  ["futuroplayer-symbol-one-color-white.svg", "entry"],
  ["page.mjs", "page"],
  ["recents.mjs", "recents"],
  ["home.mjs", "home"],
  ["locale.mjs", "locale"],
  ["icons.mjs", "icons"],
  ["libfuturo-player.mjs", "player"],
  ["saves.mjs", "saves"],
  ["states.mjs", "states"],
  ["player.css", "css"],
  ["audio-worklet.mjs", "audioWorklet"],
  ["core-protocol.mjs", "core-protocol"],
  ["pacing.mjs", "pacing"],
  ["in-process-host.mjs", "host"],
  ["core-worker.mjs", "worker"],
  ["worker-host.mjs", "worker-host"],
  ["libfuturo-a7800.mjs", "a78-module"],
  ["libfuturo-a7800.wasm", "a78-wasm"],
  ["libfuturo-nes.mjs", "nes-module"],
  ["libfuturo-nes.wasm", "nes-wasm"],
  ["libfuturo-ngpc.mjs", "ngpc-module"],
  ["libfuturo-ngpc.wasm", "ngpc-wasm"],
  ["libfuturo-gb.mjs", "gb-module"],
  ["libfuturo-gb.wasm", "gb-wasm"],
  ["libfuturo-sms.mjs", "sms-module"],
  ["libfuturo-sms.wasm", "sms-wasm"],
  ["libfuturo-md.mjs", "md-module"],
  ["libfuturo-md.wasm", "md-wasm"],
  ["libfuturo-ws.mjs", "ws-module"],
  ["libfuturo-ws.wasm", "ws-wasm"],
  // The PC Engine module is DuoSpool's published provider; it imports the last
  // two by name, so they keep their names in a renamed copy.
  ["libfuturo-pce.mjs", "pce-module"],
  ["libfuturo-pce.wasm", "pce-wasm"],
  ["candidate.mjs", "pce-candidate"],
  ["facade.mjs", "pce-facade"],
  ["NOTICE.md", "notice"],
  ["EMSCRIPTEN-AUTHORS.txt", "notice-authors"],
  ["LICENSE", "license"],
];

// The four play configurations are the shipped player's runtime ids. The
// generated package config lists only the frozen qualification ids, so the
// manifest names both.
const A78_PLAY_CONFIGURATIONS = [
  "muhtari-ntsc-play",
  "muhtari-pal-play",
  "muhtari-ntsc-play-savekey",
  "muhtari-pal-play-savekey",
];

const DEFAULT_CONFIGS = [
  join(ROOT, "build/browser-player/lib/libfuturo_webConfig.cmake"),
  join(ROOT, "build/browser-player/lib-nes/libfuturo_webConfig.cmake"),
];

// The third core is built from its own source pin by
// scripts/build-web-geosatchel.sh, which writes its identity beside the module.
const DEFAULT_NGPC = join(ROOT, "build/browser-player/geosatchel/core.json");
// The fourth, for Game Boy and Game Boy Color, by scripts/build-web-gabbaboy.sh.
const DEFAULT_GB = join(ROOT, "build/browser-player/gabbaboy/core.json");
// The fifth, for Master System and Game Gear, by scripts/build-web-cogmaster.sh.
const DEFAULT_SMS = join(ROOT, "build/browser-player/cogmaster/core.json");

// The sixth, for TurboGrafx-16 and PC Engine, by scripts/build-web-duospool.sh.
const DEFAULT_PCE = join(ROOT, "build/browser-player/duospool/core.json");

// The seventh, for Mega Drive / Genesis, by scripts/build-web-genewhip.sh.
const DEFAULT_MD = join(ROOT, "build/browser-player/genewhip/core.json");

// The eighth, for WonderSwan and Color, by scripts/build-web-awebird.sh.
const DEFAULT_WS = join(ROOT, "build/browser-player/awebird/core.json");

const sha256 = value => createHash("sha256").update(value).digest("hex");
const digestOf = file => sha256(readFileSync(file));

function readConfig(file) {
  if (!existsSync(file)) {
    throw new Error(`the generated package config is missing: ${file}`);
  }
  const text = readFileSync(file, "utf8");
  const value = name => {
    const match = text.match(new RegExp(`set\\(libfuturo_web_${name}\\s+"([^"]*)"\\)`, "s"));
    if (!match) throw new Error(`the package config is missing ${name}: ${file}`);
    return match[1];
  };
  const list = name => value(name).split(";").filter(Boolean);
  return {
    core: value("CORE"),
    version: value("CORE_VERSION"),
    sourceRevision: value("CORE_SOURCE_REVISION"),
    apiRevision: Number(value("CORE_API_REVISION")),
    abiRevision: Number(value("CORE_ABI_REVISION")),
    behaviorRevision: Number(value("CORE_BEHAVIOR_REVISION")),
    buildId: value("BUILD_ID"),
    profiles: list("PROFILE_IDS"),
    configurations: list("CONFIGURATION_IDS"),
  };
}

function moduleVersionOf(directory) {
  const file = join(directory, "libfuturo-player.mjs");
  if (!existsSync(file)) throw new Error(`the player module is missing: ${file}`);
  const match = readFileSync(file, "utf8").match(/const MODULE_VERSION = "([^"]+)";/);
  if (!match) throw new Error(`the player module has no MODULE_VERSION: ${file}`);
  return match[1];
}

/**
 * Describe every file the release folder ships. `directory` is the built
 * folder (normally build/browser-player/dist); the core identities come from
 * the two generated package configs and the three core.json records.
 */
export function buildManifest(directory,
  { configs = DEFAULT_CONFIGS, ngpc = DEFAULT_NGPC, gb = DEFAULT_GB, sms = DEFAULT_SMS,
    pce = DEFAULT_PCE, md = DEFAULT_MD, ws = DEFAULT_WS } = {}) {
  const files = ASSETS.map(([name, role]) => {
    const file = join(directory, name);
    if (!existsSync(file)) throw new Error(`the release folder is missing ${name}`);
    return { name, role, sha256: digestOf(file), bytes: statSync(file).size };
  });
  const [a78, nes] = configs.map(readConfig);
  if (a78.core !== "muhtari" || nes.core !== "nesturbator") {
    throw new Error("the package configs are not the shipped Muhtari and Nesturbator pair");
  }
  if (!existsSync(ngpc)) throw new Error(`the Neo Geo Pocket Color core identity is missing: ${ngpc}`);
  const geosatchel = JSON.parse(readFileSync(ngpc, "utf8"));
  if (geosatchel.core !== "geosatchel") throw new Error("the Neo Geo Pocket Color core is not GeoSatchel");
  if (!existsSync(gb)) throw new Error(`the Game Boy core identity is missing: ${gb}`);
  const gabbaboy = JSON.parse(readFileSync(gb, "utf8"));
  if (gabbaboy.core !== "gabbaboy") throw new Error("the Game Boy core is not GabbaBoy");
  if (!existsSync(sms)) throw new Error(`the Master System core identity is missing: ${sms}`);
  const cogmaster = JSON.parse(readFileSync(sms, "utf8"));
  if (cogmaster.core !== "cogmaster") throw new Error("the Master System core is not Cogmaster");
  if (!existsSync(pce)) throw new Error(`the PC Engine core identity is missing: ${pce}`);
  const duospool = JSON.parse(readFileSync(pce, "utf8"));
  if (duospool.core !== "duospool") throw new Error("the PC Engine core is not DuoSpool");
  if (!existsSync(md)) throw new Error(`the Mega Drive core identity is missing: ${md}`);
  const genewhip = JSON.parse(readFileSync(md, "utf8"));
  if (genewhip.core !== "genewhip") throw new Error("the Mega Drive core is not Genewhip");
  if (!existsSync(ws)) throw new Error(`the WonderSwan core identity is missing: ${ws}`);
  const awebird = JSON.parse(readFileSync(ws, "utf8"));
  if (awebird.core !== "awebird") throw new Error("the WonderSwan core is not AweBird");
  return {
    format: FORMAT,
    moduleVersion: moduleVersionOf(directory),
    entry: "index.html",
    files,
    cores: [
      { ...a78, configurations: [...a78.configurations, ...A78_PLAY_CONFIGURATIONS] },
      nes,
      geosatchel,
      gabbaboy,
      cogmaster,
      duospool,
      genewhip,
      awebird,
    ],
  };
}

/** Write the manifest atomically: a reader never sees a partial document. */
export function writeManifest(directory, manifest) {
  mkdirSync(directory, { recursive: true });
  const target = join(directory, "manifest.json");
  const temporary = `${target}.${process.pid}.tmp`;
  writeFileSync(temporary, `${JSON.stringify(manifest, null, 2)}\n`);
  renameSync(temporary, target);
  return manifest;
}

// Roles whose files an HTML page names directly, so a digested copy keeps them.
const FIXED_NAME_ROLES = new Set(["entry", "hosted", "pce-candidate", "pce-facade"]);

function digestedName(file) {
  const dot = file.name.lastIndexOf(".");
  const stem = dot > 0 ? file.name.slice(0, dot) : file.name;
  const extension = dot > 0 ? file.name.slice(dot) : "";
  return `${stem}.${file.sha256.slice(0, 16)}${extension}`;
}

/**
 * Copy a release folder into `destination`, renaming every file no page names
 * directly by its digest and rewriting the manifest. The content is untouched, so every
 * digest still matches; only the names change.
 */
export function copyDigested(source, destination) {
  const manifest = JSON.parse(readFileSync(join(source, "manifest.json"), "utf8"));
  mkdirSync(destination, { recursive: true });
  const renamed = manifest.files.map(file => {
    const name = FIXED_NAME_ROLES.has(file.role) ? file.name : digestedName(file);
    copyFileSync(join(source, file.name), join(destination, name));
    return { ...file, name };
  });
  return writeManifest(destination, { ...manifest, files: renamed });
}

const USAGE = "expected --dir <built-assets>";

function parseCliArguments(args) {
  if (args.length !== 2 || args[0] !== "--dir" || args[1].startsWith("--")) {
    throw new Error(USAGE);
  }
  return { directory: args[1] };
}

function runCli() {
  try {
    const { directory } = parseCliArguments(process.argv.slice(2));
    const manifest = writeManifest(directory, buildManifest(directory));
    process.stdout.write(`Wrote ${manifest.files.length} files to ${join(directory, "manifest.json")}\n`);
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : "Unable to write the manifest"}\n`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  runCli();
}
